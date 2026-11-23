function [Movie_Mat,ListFrame_startstop,nCut,duration,sec_per_frame] = movie2mat_v2(pn_movie, fn_movie, cut_frames)

        vidObj = VideoReader([pn_movie '\' fn_movie]);
        duration = vidObj.Duration;
        
        MOV = read(vidObj);
        if ndims(MOV)==4
            % RGB動画
            Movie_Mat = squeeze(mean(MOV,3));
        else
            % 既にグレースケール
            Movie_Mat = MOV;
        end
        nFrames = size(Movie_Mat,3);
        nCut = floor(nFrames/cut_frames);

        for id_cut = 1:nCut%modified, only 2nd cut is used
            ListFrame_startstop(:,id_cut) = [cut_frames*(id_cut-1) + 1; cut_frames*id_cut];
        end

        sec_per_frame = duration/nFrames;
end
