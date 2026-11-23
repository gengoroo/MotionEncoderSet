clear;
close all;

fn_m = mfilename('fullpath');
[pn_m, fn_m] = fileparts(fn_m);
pn_def = [];
if exist([pn_m '\datapath.mat'],'file')
    load([pn_m '\datapath.mat']);
end

try
    [file,path] = uigetfile([pn_def, '\*.czi']);
catch
    [file,path] = uigetfile('*.czi');
end

pn_def = path;
save([pn_m '\datapath.mat'],'pn_def');

%-------------------------------------------------------------------------------------
reader = BioformatsImage(fullfile(path,file));

img0 = reader.getPlane(1,1,1);
[ny,nx] = size(img0);
MOV = zeros(ny,nx,3,reader.sizeT,'like',img0);
for t = 1:102
    for c = 1:2
        MOV(:,:,c,t) = reader.getPlane(1,c,t);
    end
end

%-------------------------------------------------------------------------
% Show movie player
scr = get(groot,'ScreenSize');
h = implay(mat2gray(MOV(:,:,:,:)));
h.Parent.Name = sprintf('All Channel');
h.Parent.Position(4) = h.Parent.Position(3);
h.Parent.Position(2) = scr(4) - h.Parent.Position(4)-100;
h.Parent.Position(1) = 0;
nCh = size(MOV,3);
for id_ch = 1:nCh
    h = implay(mat2gray(MOV(:,:,id_ch,:)));
    h.Parent.Name = sprintf('Channel %d', id_ch);
    h.Parent.Position(4) = h.Parent.Position(3);
    h.Parent.Position(2) = scr(4) - h.Parent.Position(4)-100;
    h.Parent.Position(1) = (id_ch)*h.Parent.Position(3);
end
%----------------------------------------------------------------------
fprintf('MOV size is [%d, %d, %dCh, %dFrames]\n',size(MOV,1),size(MOV,2),size(MOV,3),size(MOV,4));
ListCh = input('Type Ch list for analysis\n');
%----------------------------------------------------------------------
nPixBlock = input('nPix of one block\n');
nFrameBlock = input('How many frames are imported [from 1st], just enter = all frames\n');
if isempty(nFrameBlock)
    nFrameBlock = size(MOV,4);
end
%----------------------------------------------------------------------
tag = input('Add tag for filenames\n','s');
tag = [tag, '_'];
%----------------------------------------------------------------------

for id_ch = 1:numel(ListCh)
    ch_analyze = ListCh(id_ch);
    [ListActiveIdx{id_ch}, AveMap{id_ch}, AvedMap{id_ch}] = idx_active_block(MOV, ch_analyze, nPixBlock, nFrameBlock);
    fprintf('Active block of Ch%d is %d\n', ch_analyze, ListActiveIdx{id_ch});
end

% Common within all CHs
idx_integ = ListActiveIdx{1};
for k = 2:numel(ListActiveIdx)
    idx_integ = intersect(idx_integ,ListActiveIdx{k});
end
fprintf('Intersect of active blocks are %d\n', idx_integ);

for id_ch = 1:numel(ListCh)
    ch_analyze = ListCh(id_ch);

    [row, col] = ind2sub(size(AvedMap{id_ch}), idx_integ);
    Pos = [row(:), col(:)];
    Pos(:,1) = size(AvedMap{id_ch},1) -  Pos(:,1) +1;%1次元目反転
    
    %-------------------------------------------------------------------------------------
    nFrame = size(MOV,4);
    blockH = nPixBlock;
    blockW = nPixBlock;
    nRow = floor(size(MOV,1)/blockH);
    nCol = floor(size(MOV,2)/blockW);
    
    %figure(h_ave); hold on;
    for id_pos = 1:size(Pos,1)
        r = Pos(id_pos,1);
        c = Pos(id_pos,2); 
    
        if (r*blockH <= size(MOV,1))&&(c*blockH <= size(MOV,2))
            MOV_split(:,:,:,id_pos) = ...
            MOV((r-1)*blockH+1:r*blockH,...
                (c-1)*blockW+1:c*blockW,ch_analyze,1:min(nFrame,nFrameBlock));
        end
        %text((c-1)*blockW+1,size(MOV,1)-(r-1)*blockH+1,[num2str(id_pos) ':' num2str(Pos(id_pos,:))],'Color','w');
        %text(c*blockW,size(MOV,1)-r*blockH,[num2str(id_pos)],'Color','w');%左右反転上下逆転
    end
    
    %-------------------------------------------------------------------------------------
    % 保存先フォルダ
    outDir = [path '\' file(1:end-4) 'SplCh' num2str(ch_analyze)];
    if ~exist(outDir,'dir')
        mkdir(outDir);
    end
    
    fps = 30; % フレームレート(適宜変更)
    for id_pos = 1:size(MOV_split,4)
    
        % 動画データ取得
        movieData = double(MOV_split(:,:,:,id_pos));
        % 動画全体で輝度範囲を決定
        vmin = min(movieData(:));
        vmax = max(movieData(:));
    
        % AVIファイル作成
        outFile = fullfile(outDir, sprintf([tag, 'MOV_%03d.avi'], id_pos));
    
        v = VideoWriter(outFile,'Motion JPEG AVI');
        v.FrameRate = fps;
        open(v);
    
        % 各フレームを書き込み
        for f = 1:size(movieData,3)
    
            frame = movieData(:,:,f);
            % 0-1へ正規化
            if vmax > vmin
                frame = (frame - vmin) / (vmax - vmin);
            else
                frame = zeros(size(frame));
            end
            frame = max(0,min(1,frame));
    
            frame = uint8(frame * 255);
            writeVideo(v, frame);
    
        end
        close(v);
        fprintf('Saved: %s\n', outFile);
    
    end
    disp('All movies exported.');
end


function [idx_integ, AveMap, AvedMap] = idx_active_block(MOV, ch_analyze, nPixBlock, nFrameBlock)

        MOV = MOV(:,:,:,1:nFrameBlock);

        dMOV = MOV(:,:,:,2:end) - MOV(:,:,:,1:end-1);
        AvedMOV = mean(abs(dMOV),4);
        %h_ave_d=figure('Name','AvedMOV');imagesc(AvedMOV(:,:,1));colorbar;
        AveMOV = mean((MOV),4);
        %h_ave=figure('Name','AveMOV');imagesc(AveMOV(:,:,1));colorbar;
    
        img = double(AvedMOV(:,:,ch_analyze));
        AvedMap = blockproc(img,[nPixBlock nPixBlock], @(block) mean(block.data(:)));
        %figure('Name','mean(diff Pix)');imagesc(AvedMap);colorbar;
        
        img = double(AveMOV(:,:,ch_analyze));
        AveMap = blockproc(img,[nPixBlock nPixBlock], @(block) mean(block.data(:)));
        %figure('Name','mean(Pix)');imagesc(AveMap);colorbar;
        
        AvedMap_thre = AvedMap;
        Values_diffave =AvedMap(:);
        thre_diff = mean(Values_diffave) + 0.5*std(Values_diffave);
        %figure;hist(Values_diffave);hold on;plot(thre_diff,0,'r*');title('AvePixDiff');
        AvedMap_thre(AvedMap_thre<thre_diff) = 0;
        %figure('Name','mean(diff Pix over ther)');imagesc(AvedMap_thre);colorbar;
        idx_diff = find(AvedMap >= thre_diff);
        
        AveMap_thre = AveMap;
        Values_ave =AveMap(:);
        thre_int = mean(Values_ave) + 0.3*std(Values_ave);
        %figure;hist(Values_ave);hold on;plot(thre_int,0,'r*');title('AvePix');
        AveMap_thre(AveMap_thre<thre_int) = 0;
        %figure('Name','mean(Pix) over thre');imagesc(AveMap_thre);colorbar;
        idx_int = find(AveMap >= thre_int);
        
        idx_integ = intersect(idx_diff, idx_int);
        %----------------------------------------------------------------------
end