%TiffStackChanger
function pn_output = f_TiffStackChanger(pn_tiff,varargin)
pn_output = [];

fprintf('Copying output images to DeepLearning folder\n');
tag = [];
yn_pn_export_3Ch = 'n';
for ii = 1:nargin-1
    if strcmp('pn_label',varargin{ii})
        pn_label = varargin{ii+1};
    end
    if strcmp('pn_export_3Ch',varargin{ii})
        pn_export_3Ch = varargin{ii+1};
        yn_pn_export_3Ch = 'y';
    end
    if strcmp('selector',varargin{ii})
        selector = varargin{ii+1};
    end
end

%TiffStackChanger
FileList = dir(fullfile(pn_tiff,'*tif'));
V = tiffreadVolume([FileList(1).folder '\' FileList(1).name]);
fprintf('Dim of image is %s, Last is Ch number\n',num2str(size(V)));

%selector = input('1: XYT 2: XY3Ch x 3 files  3: XY1Ch x 9 files 4: XY1Ch in 3x3 grid bigimage  []=3 \n');
if isempty(selector)
    selector = 3;
end

switch selector 
    case {3, 4}
        if ~exist('pn_label','var')
            pn_label = input('Type pn_label\n','s');
        end
end

%WaitMessage = parfor_wait(numel(FileList), 'Waitbar', true);
for id_file = 1:numel(FileList)
    %WaitMessage.Send;

    pn = FileList(id_file).folder;
    fn = FileList(id_file).name;
    V = tiffreadVolume([pn '\' fn]);

    % avoid parfor warning
    V_write = [];
    pn_parent = '';
    pn_current = '';
    im_copy_dim1cat = [];
    im_copy_dim12cat = [];

    if rem(id_file,100)==0
        fprintf('File @%d percentile block processed\n',round(100*id_file/numel(FileList)));
    end

    switch selector
        case 1 
            V_write = reshape(V,size(V,1),size(V,2),[]);% YxXxnCh
            pn_save_case1 = [pn, '\' num2str(size(V_write,2)*size(V_write,3))  'Chx1'];
            if ~isfolder(pn_save_case1)
                mkdir(pn_save_case1);
            end
            for id_slice = 1:size(V_write,3)
                if id_slice == 1
                    imwrite(V_write(:,:,id_slice),[pn_save_case1 '\' fn]);
                else
                    imwrite(V_write(:,:,id_slice),[pn_save_case1 '\' fn],'WriteMode','Append');
                end
            end

        case 2
            nSlice = size(V,3);
            for id_slice = 1:nSlice
                pn_save_case2 = [pn, '\SliceOf3ch' num2str(id_slice)];
                if ~isfolder(pn_save_case2)
                    mkdir(pn_save_case2);
                end
                V_write = reshape(V(:,:,id_slice,:),size(V,1),size(V,2),[]);% YxXx2
                imwrite(V_write,[pn_save_case2 '\' fn]);
            end

        case 3
            if ~contains(pn,'offmatch')&&~contains(pn,'maxoffcc')
                nSlice = size(V,3)*size(V,4);
                for id_slice = 1:nSlice
                    [pn_parent, pn_current] = fileparts(pn);
                    pn_save_case3 = [pn_parent '\' pn_current '\SliceOf1Ch' num2str(id_slice) '\' pn_label];
                    if ~isfolder(pn_save_case3)
                        mkdir(pn_save_case3);
                    end
                    id_a = ceil(id_slice/size(V,3));
                    %id_b = rem(id_slice,size(V,3)) + 1;
                    id_b = rem(id_slice - 1,size(V,3)) + 1;%2026.12.10 correction
                    %V_write = V(:,:,id_a,id_b);
                    V_write = V(:,:,id_b,id_a);
                    imwrite(V_write,[pn_save_case3 '\' fn]);
                end
    
                if id_file == numel(FileList)%2026.12.10 copy completed folder after the last loop
                    if yn_pn_export_3Ch == 'y'
                        if ~isfolder([pn_export_3Ch '\' pn_current])
                            mkdir([pn_export_3Ch '\' pn_current]);
                        end
                        for id_slice = 1:nSlice
                            copyfile([pn_parent '\' pn_current '\SliceOf1Ch' num2str(id_slice)], [pn_export_3Ch, '\', pn_current, '\SliceOf1Ch' num2str(id_slice)]);
                        end
                    end
                    pn_output = [pn_export_3Ch, '\', pn_current];
                end
            else
                % offmatch folder -----------------------------------------
                if id_file == numel(FileList)%2026.12.10 copy completed folder after the last loop
                    [pn_parent, pn_current] = fileparts(pn);
                    if yn_pn_export_3Ch == 'y'
                        if ~isfolder([pn_export_3Ch,'\' pn_current '\SliceOf1Ch1\all'])
                            mkdir([pn_export_3Ch,'\' pn_current '\SliceOf1Ch1\all']);
                        end
                        copyfile([pn_parent '\' pn_current], [pn_export_3Ch,'\' pn_current '\SliceOf1Ch1\all']);
                    end
                    pn_output = [pn_export_3Ch, '\', pn_current];
                end
                % ---------------------------------------------------------
            end
            
        case 4
            pn_save_case4 = [pn, '\' num2str(size(V,3)) 'Chx' num2str(size(V,3)) 'Ch_BigImage\' pn_label];
            if ~isfolder(pn_save_case4)
                mkdir(pn_save_case4);
            end
            gridsize = 5;
            V_write = zeros([size(V,1)*size(V,3), size(V,2)*size(V,4)]);

            [X,Y] = meshgrid(1:size(V,1)/gridsize, 1:size(V,2)/gridsize);
            StartX = (size(V,3)*gridsize*(X-1) + 1);
            StartY = (size(V,4)*gridsize*(Y-1) + 1);
            StopX = (size(V,3)*gridsize*(X));
            StopY = (size(V,4)*gridsize*(Y));

            for id_block1 = 1:size(V,1)/gridsize
                for id_block2 = 1:size(V,2)/gridsize
                    for id_ch = 1:size(V,3)
                        for id_stack = 1:size(V,4)
                            ReadDim1range = (gridsize*(id_block1-1)+1):gridsize*id_block1;
                            ReadDim2range = (gridsize*(id_block2-1)+1):gridsize*id_block2;
                            im_copy = reshape(V(ReadDim1range,ReadDim2range,id_ch,id_stack),gridsize, gridsize);
                            if id_stack == 1
                                im_copy_dim1cat = im_copy;
                            else
                                im_copy_dim1cat = cat(1, im_copy_dim1cat,im_copy);
                            end
                        end
                        if id_ch == 1
                            im_copy_dim12cat = im_copy_dim1cat;
                        else
                            im_copy_dim12cat = cat(2,im_copy_dim12cat,im_copy_dim1cat);
                        end
                    end
                    V_write(StartX(id_block1,id_block2):StopX(id_block1,id_block2), StartY(id_block1,id_block2):StopY(id_block1,id_block2)) = im_copy_dim12cat;
                end
            end
            imwrite(uint8(round(V_write)),[pn_save_case4 '\' fn]);
    end
end
%WaitMessage.Destroy